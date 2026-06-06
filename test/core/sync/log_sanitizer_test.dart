import 'package:islamic_amal_tracker_v2/core/auth/application/auth_notifier.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_state.dart';
import 'dart:convert';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/phase6_manual_push_controller.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';
import 'package:islamic_amal_tracker_v2/core/utils/log_sanitizer.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_provider.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';

class _MockAuthNotifier extends AuthNotifier {
  @override
  AuthState build() => const AuthInitial();
}

void main() {
  group('LogSanitizer', () {
    test('sanitizeString redacts sensitive tokens and secrets', () {
      final jwt =
          'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiIxMjM0NTY3ODkwIiwibmFtZSI6IkpvaG4gRG9lIiwiaWF0IjoxNTE2MjM5MDIyfQ.SflKxwRJSMeKKF2QT4fwpMeJf36POk6yJV_adQssw5c';
      final secret = 'sb_secret_token_12345_xyz';

      final input = 'Error: failed with JWT: $jwt and secret: $secret';
      final output = LogSanitizer.sanitizeString(input);

      expect(output, isNot(contains(jwt)));
      expect(output, isNot(contains(secret)));
      expect(output, contains('<redacted_jwt>'));
      expect(output, contains('<redacted_secret>'));
    });

    test('sanitizeString redacts key-value sensitive query/JSON values', () {
      final inputs = [
        'access_token=foo-bar-baz123',
        'refresh_token=refresh-123',
        'apikey: api-key-value',
        'authorization: Bearer token123',
        'password: myPassword123',
        'otp: 123456',
        'email_confirmation_token=token-xyz-abc',
      ];

      for (final input in inputs) {
        final sanitized = LogSanitizer.sanitizeString(input);
        expect(sanitized, contains('<redacted>'));
        expect(sanitized, isNot(contains('foo-bar-baz123')));
        expect(sanitized, isNot(contains('refresh-123')));
        expect(sanitized, isNot(contains('api-key-value')));
        expect(sanitized, isNot(contains('token123')));
        expect(sanitized, isNot(contains('myPassword123')));
        expect(sanitized, isNot(contains('123456')));
        expect(sanitized, isNot(contains('token-xyz-abc')));
      }
    });

    test('sanitizeString redacts magic links', () {
      final link = 'https://example.com/verify?token=abc-123&type=magiclink';
      final output = LogSanitizer.sanitizeString('Please click: $link');

      expect(output, isNot(contains(link)));
      expect(output, contains('<redacted_magic_link>'));
    });

    test(
      'sanitizeString redacts json-like blocks containing sensitive keys',
      () {
        final payload =
            '{"id": 1, "note": "private note details", "text": "normal"}';
        final output = LogSanitizer.sanitizeString(
          'Received payload: $payload',
        );

        expect(output, isNot(contains('private note details')));
        expect(output, contains('<redacted_json_payload>'));
      },
    );

    test(
      'sanitizeMap redacts note, reflection, and gunah fields for general tables',
      () {
        final inputMap = {
          'id': '123',
          'user_id': 'user-1',
          'note': 'This is a private note for prayer',
          'reflection': 'I felt very focused today.',
          'gunah_details': 'sins list',
          'nested': {'privateNote': 'secret', 'regular': 'public'},
        };

        final sanitized = LogSanitizer.sanitizeMap(inputMap);

        expect(sanitized['id'], '123');
        expect(sanitized['user_id'], 'user-1');
        expect(sanitized['note'], '[REDACTED]');
        expect(sanitized['reflection'], '[REDACTED]');
        expect(sanitized['gunah_details'], '[REDACTED]');
        expect(sanitized['nested']['privateNote'], '[REDACTED]');
        expect(sanitized['nested']['regular'], 'public');
      },
    );

    test(
      'sanitizeMap for reflection_logs strictly preserves allowed metadata only',
      () {
        final inputMap = {
          'id': 'abc',
          'remote_id': 'remote-abc',
          'user_id': 'user-abc',
          'reflection': 'Extremely private reflection content',
          'note': 'Some private notes',
          'custom_unsupported_field': 'sensitive data',
          'version': 3,
        };

        final sanitized = LogSanitizer.sanitizeMap(
          inputMap,
          tableName: 'reflection_logs',
        );

        expect(sanitized['id'], 'abc');
        expect(sanitized['remote_id'], 'remote-abc');
        expect(sanitized['user_id'], 'user-abc');
        expect(sanitized['version'], 3);
        expect(sanitized['reflection'], '[REDACTED]');
        expect(sanitized['note'], '[REDACTED]');
        expect(sanitized['custom_unsupported_field'], '[REDACTED]');
      },
    );
  });

  group('Sync Diagnostics Redaction Integration', () {
    late AppDatabase database;
    late ProviderContainer container;

    setUp(() {
      database = AppDatabase.forTesting(NativeDatabase.memory());
      container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          authNotifierProvider.overrideWith(_MockAuthNotifier.new),
        ],
      );
    });

    tearDown(() async {
      container.dispose();
      await database.close();
    });

    test(
      'exportRestoreDiagnostics and diagnostics state are redacted and sanitized',
      () async {
        final jwt =
            'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiIxMjM0NTY3ODkwIiwibmFtZSI6IkpvaG4gRG9lIiwiaWF0IjoxNTE2MjM5MDIyfQ.SflKxwRJSMeKKF2QT4fwpMeJf36POk6yJV_adQssw5c';

        // 1. Insert a failed outbox operation with sensitive error message
        await database
            .into(database.syncOutbox)
            .insert(
              SyncOutboxCompanion.insert(
                id: const Value('10000000-0000-4000-8000-000000000001'),
                operationId: const Value(
                  '20000000-0000-4000-8000-000000000001',
                ),
                recordTableName: SyncTableNames.trackerItems,
                recordRemoteId: '30000000-0000-4000-8000-000000000001',
                operationType: SyncOperationTypes.upsert,
                payloadJson:
                    '{"id":"30000000-0000-4000-8000-000000000001","title":"Secret title","note":"extremely private note content"}',
                baseVersion: const Value(1),
                createdAt: Value(DateTime.utc(2026, 6, 1)),
                status: const Value(SyncOutboxStatuses.failed),
                lastAttemptAt: Value(DateTime.utc(2026, 6, 1, 12)),
                errorMessage: Value('Sync failed: Authorization Bearer $jwt'),
              ),
            );

        // 2. Set metadata values
        final metadataDao = SyncMetadataDao(database);
        await metadataDao.setValue(
          SyncMetadataKeys.currentUserId,
          'user-12345',
        );
        await metadataDao.setValue(SyncMetadataKeys.deviceId, 'device-abcde');
        await metadataDao.setValue(
          SyncMetadataKeys.lastBootstrapRestoreError,
          'Bootstrap failed with token $jwt',
        );

        // 3. Load controller
        final notifier = container.read(
          phase6ManualPushControllerProvider.notifier,
        );
        final state = await container.read(
          phase6ManualPushControllerProvider.future,
        );

        // 4. Verify diagnostic state is sanitized
        expect(state.counts.failed, 1);
        expect(state.currentUserId, 'user-12345');
        expect(state.deviceId, 'device-abcde');
        expect(state.diagnostics.lastSafeErrorMessage, isNot(contains(jwt)));
        expect(
          state.diagnostics.lastSafeErrorMessage,
          contains('<redacted_jwt>'),
        );

        expect(state.lastBootstrapRestoreError, isNot(contains(jwt)));
        expect(state.lastBootstrapRestoreError, contains('<redacted_jwt>'));

        // 5. Verify exported JSON does not contain token or notes
        final exportedJsonStr = await notifier.exportRestoreDiagnostics();
        final exported = jsonDecode(exportedJsonStr) as Map<String, dynamic>;

        expect(exported['currentUserId'], 'user-12345');
        expect(exported['deviceId'], 'device-abcde');
        expect(
          exported['pendingOutboxCount'],
          0,
        ); // status is failed, not pending
        expect(exported['lastBootstrapRestoreError'], isNot(contains(jwt)));
        expect(
          exported['lastBootstrapRestoreError'],
          contains('<redacted_jwt>'),
        );

        // Ensure no private note or tokens leaked in the export
        expect(exportedJsonStr, isNot(contains(jwt)));
        expect(exportedJsonStr, isNot(contains('Secret title')));
        expect(exportedJsonStr, isNot(contains('private note content')));
      },
    );
  });
}
