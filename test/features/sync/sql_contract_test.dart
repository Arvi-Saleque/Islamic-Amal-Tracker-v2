import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SQL Contract Alignment Test', () {
    test('sync_push_v1_phase9h_base must adhere to strict schemas', () {
      final file = File(
        'supabase/migrations/0042_phase13_final_payload_contract_cleanup.sql',
      );
      expect(
        file.existsSync(),
        isTrue,
        reason: 'Migration 0041 file must exist',
      );

      final sql = file.readAsStringSync().toLowerCase();

      // The function must be completely scrubbed of old Kaza schema references.
      expect(
        sql.contains('kaza_tracker_remote_id'),
        false,
        reason: 'Function MUST NOT contain "kaza_tracker_remote_id"',
      );

      // Must NOT contain old/invalid references
      final forbiddenTerms = [
        'kaza_tracker_id',
        'total_kaza_count',
        'start_date',
        'reading_logs_user_reading_item_remote_local_date_key',
        'reading_items author',
        'reading_items total_pages',
        'reading_items cover_image_path',
        'reading_logs pages_read',
        'reading_logs duration_seconds',
        'reading_logs notes',
        'reading_item_local_id',
        'reading_item_remote_id',
      ];

      for (final term in forbiddenTerms) {
        expect(
          sql.contains(term),
          isFalse,
          reason: 'Function MUST NOT contain "$term"',
        );
      }

      // Must contain current valid references
      final requiredTerms = [
        'sync_phase6_try_uuid',
        'sync_phase6_try_timestamptz',
        'sync_phase6_rejected_operation',
        'sync_phase6_row_state',
        'sync_phase6_accepted_operation',
      ];

      for (final term in requiredTerms) {
        expect(
          sql.contains(term),
          isTrue,
          reason: 'Function MUST contain "$term"',
        );
      }
      // New assertions for Phase 13 Final (0042)

      // dua_user_states
      expect(
        sql.contains('is_bookmarked'),
        false,
        reason: 'Must not contain is_bookmarked',
      );
      expect(
        sql.contains('last_read_at'),
        false,
        reason: 'Must not contain last_read_at',
      );
      expect(
        sql.contains('read_count'),
        false,
        reason: 'Must not contain read_count',
      );
      expect(
        sql.contains('dua_user_states_user_dua_id_key'),
        false,
        reason: 'Must use dua_user_states_user_dua_key',
      );
      expect(
        sql.contains('dua_user_states_user_dua_key'),
        true,
        reason: 'Must use dua_user_states_user_dua_key',
      );
      expect(
        sql.contains('is_favorite'),
        true,
        reason: 'Must contain is_favorite',
      );
      expect(
        sql.contains('personal_note'),
        true,
        reason: 'Must contain personal_note',
      );

      // reading_items
      expect(
        RegExp(
          r"table_name = 'reading_items' and k in \([^\)]*is_completed[^\)]*\)",
        ).hasMatch(sql),
        false,
        reason: 'reading_items must not contain is_completed',
      );
      expect(
        RegExp(
          r"table_name = 'reading_items' and k in \([^\)]*description[^\)]*\)",
        ).hasMatch(sql),
        true,
        reason: 'reading_items must contain description',
      );

      // Numeric precision
      expect(
        RegExp(r"target_value.*?::integer").hasMatch(sql),
        false,
        reason: 'target_value must not be cast to ::integer',
      );
      expect(
        RegExp(r"completed_value.*?::integer").hasMatch(sql),
        false,
        reason: 'completed_value must not be cast to ::integer',
      );
    });
  });
}
