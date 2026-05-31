import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_notification_service.dart';

void main() {
  test(
    'notification migration flags use sync metadata, not app settings',
    () async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);
      final service = ReminderNotificationService(database: database);

      expect(await service.needsBeepChannelMigrationV5(), isTrue);
      expect(await service.needsDefaultSoundChannelMigrationV6(), isTrue);

      await service.markBeepChannelMigrationV5Done();
      await service.markDefaultSoundChannelMigrationV6Done();

      expect(await service.needsBeepChannelMigrationV5(), isFalse);
      expect(await service.needsDefaultSoundChannelMigrationV6(), isFalse);
      expect(await database.select(database.appSettings).get(), isEmpty);
      expect(
        await SyncMetadataDao(
          database,
        ).getValue('reminder_beep_channel_migration_v5_done'),
        'true',
      );
      expect(
        await SyncMetadataDao(
          database,
        ).getValue('reminder_default_sound_channel_migration_v6_done'),
        'true',
      );
    },
  );
}
