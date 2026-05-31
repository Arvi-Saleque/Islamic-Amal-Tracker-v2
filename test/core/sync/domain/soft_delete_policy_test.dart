import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/soft_delete_policy.dart';

void main() {
  group('DefaultSoftDeletePolicy', () {
    const policy = DefaultSoftDeletePolicy();

    test('prayer_logs must use soft delete', () {
      expect(policy.isSyncableTable('prayer_logs'), isTrue);
      expect(policy.mustUseSoftDelete('prayer_logs'), isTrue);
      expect(policy.deletedAtColumnFor('prayer_logs'), 'deleted_at');
      expect(policy.localDeletedAtFieldName('prayer_logs'), 'deletedAt');
    });

    test('tracker_items must use soft delete', () {
      expect(policy.mustUseSoftDelete('tracker_items'), isTrue);
    });

    test('reminder_rules must use soft delete', () {
      expect(policy.mustUseSoftDelete('reminder_rules'), isTrue);
    });

    test(
      'app_settings explicitly uses soft delete for user-scoped app state',
      () {
        expect(policy.mustUseSoftDelete('app_settings'), isTrue);
      },
    );

    test(
      'optional cache tables are not required to use soft delete by default',
      () {
        expect(policy.isSyncableTable('prayer_time_cache'), isTrue);
        expect(policy.mustUseSoftDelete('prayer_time_cache'), isFalse);
        expect(policy.mustUseSoftDelete('habit_insight_cache'), isFalse);
        expect(policy.mustUseSoftDelete('widget_snapshot_cache'), isFalse);
      },
    );
  });
}
