import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The fields the server's push function accepts for each table (live
/// public.sync_push_v1_phase9h_base, read 2026-11-27, with migration 0071).
/// A field the server does not know makes it refuse the whole operation:
/// `session_counts_json` and `session_values_json` stopped every dhikr and
/// reading log from syncing for five months (2026-06 to 2026-11).
///
/// Adding a field to a payload below: add it to the server function first
/// (a migration like 0071), then here.
const _common = {
  'remote_id',
  'remoteId',
  'created_at',
  'createdAt',
  'updated_at',
  'updatedAt',
  'deleted_at',
  'deletedAt',
  'version',
};

const _serverFields = <String, Set<String>>{
  'dhikr_logs': {
    'local_date', 'log_date', 'count', 'target_count', 'logged_at',
    'completed_at', 'completed_count', 'current_count', 'session_count',
    'note', 'metadata_json', 'tracker_item_remote_id', 'trackerItemRemoteId',
    'tracker_item_id', 'tracker_item_local_id', 'trackerItemLocalId',
    'dhikr_item_remote_id', 'dhikrItemRemoteId', 'dhikr_item_id',
    'dhikr_item_local_id', 'dhikrItemLocalId', 'is_completed',
    'session_counts_json', // 0071
  },
  'reading_logs': {
    'local_date', 'log_date', 'amount', 'completed_value', 'target_value',
    'unit', 'duration_minutes', 'logged_at', 'completed_at', 'reading_type',
    'source_name', 'start_reference', 'end_reference', 'note',
    'metadata_json', 'tracker_item_remote_id', 'trackerItemRemoteId',
    'tracker_item_id', 'tracker_item_local_id', 'trackerItemLocalId',
    'reading_item_id',
    'session_values_json', // 0071
  },
  'daily_amal_logs': {
    'local_date',
    'is_completed',
    'logged_value',
    'completed_value',
    'logged_at',
    'completed_at',
    'note',
    'metadata_json',
    'tracker_item_remote_id',
    'trackerItemRemoteId',
    'tracker_item_id',
    'tracker_item_local_id',
    'trackerItemLocalId',
  },
  'prayer_logs': {
    'local_date',
    'prayer_key',
    'fard_rakat',
    'fard_status',
    'punctuality_status',
    'jamaat_status',
    'sunnah_before_rakat',
    'sunnah_before_status',
    'sunnah_after_rakat',
    'sunnah_after_status',
    'witr_rakat',
    'witr_status',
    'is_jumuah',
    'jumuah_status',
    'status',
    'logged_at',
    'is_jamaah',
    'note',
    'completed_at',
    'is_archived',
    'metadata_json',
  },
  'kaza_logs': {
    'prayer_name',
    'local_date',
    'log_date',
    'count',
    'note',
    'logged_at',
    'metadata_json',
  },
  'kaza_trackers': {
    'prayer_name',
    'pending_count',
    'completed_count',
    'daily_target',
    'metadata_json',
  },
  'app_settings': {'key', 'value', 'metadata_json'},
  'dua_user_states': {
    'dua_id',
    'is_favorite',
    'personal_note',
    'metadata_json',
  },
};

/// Table: the mapper file and its payload method.
const _mappers = <String, (String, String)>{
  'dhikr_logs': (
    'lib/src/features/tracker/data/sync/dhikr_sync_mapper.dart',
    'toPayload',
  ),
  'reading_logs': (
    'lib/src/features/tracker/data/sync/reading_sync_mapper.dart',
    'toPayload',
  ),
  'daily_amal_logs': (
    'lib/src/features/tracker/data/sync/daily_amal_sync_mapper.dart',
    'toPayload',
  ),
  'prayer_logs': (
    'lib/src/features/prayer/data/sync/prayer_sync_mapper.dart',
    'toPayload',
  ),
  'kaza_logs': (
    'lib/src/features/prayer/data/sync/kaza_sync_mapper.dart',
    'logToPayload',
  ),
  'kaza_trackers': (
    'lib/src/features/prayer/data/sync/kaza_sync_mapper.dart',
    'trackerToPayload',
  ),
  'app_settings': (
    'lib/src/features/settings/data/sync/settings_sync_mapper.dart',
    'toPayload',
  ),
  'dua_user_states': (
    'lib/src/features/dua/data/sync/dua_user_state_sync_mapper.dart',
    'toPayload',
  ),
};

/// The keys of the map literal [method] returns in [path].
Set<String> _payloadKeys(String path, String method) {
  final source = File(path).readAsStringSync().replaceAll('\r\n', '\n');
  final start = source.indexOf(' $method(');
  expect(start, isNonNegative, reason: 'no $method in $path');
  final rest = source.substring(start);
  final end = rest.indexOf('\n  }\n');
  final body = end > 0 ? rest.substring(0, end) : rest;
  return {
    for (final match in RegExp(
      r"^\s*'([a-zA-Z_]+)':",
      multiLine: true,
    ).allMatches(body))
      match.group(1)!,
  };
}

void main() {
  for (final entry in _mappers.entries) {
    test('${entry.key}: the app sends only fields the server accepts', () {
      final (path, method) = entry.value;
      final keys = _payloadKeys(path, method);
      expect(keys, isNotEmpty, reason: 'no payload keys read');
      final unknown = keys
          .where(
            (key) =>
                !_common.contains(key) &&
                !_serverFields[entry.key]!.contains(key),
          )
          .toList();
      expect(
        unknown,
        isEmpty,
        reason:
            'The server would refuse every ${entry.key} operation. Add these '
            'to the push function (a migration) and to this test first.',
      );
    });
  }
}
