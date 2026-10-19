import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/id_generator.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_notification_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/presentation/controllers/reminder_sheet_submit_controller.dart';

import '../../helpers/tracker_repository_test_factory.dart';

class _RecordingNotificationService extends ReminderNotificationService {
  _RecordingNotificationService(AppDatabase database)
    : super(database: database, plugin: FlutterLocalNotificationsPlugin());

  final scheduled = <ReminderRule>[];
  final cancelled = <ReminderRule>[];

  @override
  Future<bool> requestNotificationPermission() async => true;

  @override
  Future<void> scheduleReminder(ReminderRule rule) async {
    scheduled.add(rule);
  }

  @override
  Future<void> cancelReminder(ReminderRule rule) async {
    cancelled.add(rule);
  }
}

/// The reminders list hands the switch its current (disabled) rule. Turning it
/// back on must schedule the rule as stored, otherwise the schedulers see
/// `isEnabled == false` and silently skip it.
void main() {
  late AppDatabase database;
  late ReminderRepository repository;
  late _RecordingNotificationService service;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    final idGenerator = IdGenerator();
    final outboxWriter = SyncOutboxWriter(SyncOutboxDao(database));
    final deviceIdService = SyncDeviceIdService(
      SyncMetadataDao(database),
      localStore: MemorySyncDeviceIdLocalStore(),
    );
    repository = ReminderRepository(
      database: database,
      idGenerator: idGenerator,
      trackerRepository: buildTestTrackerRepository(
        database: database,
        idGenerator: idGenerator,
        outboxWriter: outboxWriter,
        deviceIdService: deviceIdService,
      ),
      outboxWriter: outboxWriter,
      deviceIdService: deviceIdService,
    );
    service = _RecordingNotificationService(database);
  });

  tearDown(() async {
    await database.close();
  });

  Future<WidgetRef> pumpRef(WidgetTester tester) async {
    late WidgetRef capturedRef;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          reminderRepositoryProvider.overrideWithValue(repository),
          reminderNotificationServiceProvider.overrideWithValue(service),
        ],
        child: Consumer(
          builder: (context, ref, _) {
            capturedRef = ref;
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    return capturedRef;
  }

  testWidgets('turning a disabled reminder back on schedules it', (
    tester,
  ) async {
    final ref = await pumpRef(tester);
    final controller = ReminderSheetSubmitController(ref);

    final disabledRule = (await tester.runAsync(() async {
      final saved = await repository.saveFixedTimeReminder(
        targetType: ReminderTargetType.custom,
        targetId: 'toggle_test',
        title: 'Tahajjud',
        hour: 3,
        minute: 30,
      );
      await controller.toggleEnabled(saved, false);
      return repository.getRuleForTarget(
        targetType: ReminderTargetType.custom,
        targetId: 'toggle_test',
      );
    }))!;
    expect(disabledRule.isEnabled, isFalse);
    expect(service.cancelled.single.id, disabledRule.id);

    await tester.runAsync(() => controller.toggleEnabled(disabledRule, true));

    final scheduled = service.scheduled.single;
    expect(scheduled.id, disabledRule.id);
    expect(scheduled.isEnabled, isTrue);
  });

  test('toggleReminderEnabled returns the stored rule', () async {
    final saved = await repository.saveFixedTimeReminder(
      targetType: ReminderTargetType.custom,
      targetId: 'toggle_return_test',
      title: 'Duha',
      hour: 9,
      minute: 0,
    );

    final disabled = await repository.toggleReminderEnabled(saved.id, false);
    expect(disabled?.isEnabled, isFalse);
    expect(disabled?.version, saved.version + 1);

    final enabled = await repository.toggleReminderEnabled(saved.id, true);
    expect(enabled?.isEnabled, isTrue);

    expect(await repository.toggleReminderEnabled('missing', true), isNull);
  });
}
