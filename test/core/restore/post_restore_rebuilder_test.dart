import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/restore/application/post_restore_rebuilder_provider.dart';
import 'package:islamic_amal_tracker_v2/core/restore/domain/post_restore_rebuilder.dart';

void main() {
  group('DefaultPostRestoreRebuilder', () {
    test('handles missing optional services safely', () async {
      var providerInvalidated = false;
      var dashboardRebuilt = false;
      final rebuilder = DefaultPostRestoreRebuilder(
        providerInvalidator: () => providerInvalidated = true,
        dashboardRebuilder: () => dashboardRebuilt = true,
        shouldRefreshWidgets: () => true,
      );

      final result = await rebuilder.rebuildAfterBootstrapRestore();

      expect(result.providerInvalidationDone, isTrue);
      expect(result.dashboardRebuilt, isTrue);
      expect(result.widgetsRefreshed, isFalse);
      expect(result.remindersRescheduled, isFalse);
      expect(result.prayerAlarmsRescheduled, isFalse);
      expect(providerInvalidated, isTrue);
      expect(dashboardRebuilt, isTrue);
      expect(result.warnings, contains('Widget refresh hook is unavailable.'));
      expect(
        result.warnings,
        contains(
          'Habit insight rebuild hook is unavailable; cache will refresh lazily.',
        ),
      );
    });

    test('widget refresh service is invoked where available', () async {
      var widgetCalls = 0;
      final rebuilder = DefaultPostRestoreRebuilder(
        providerInvalidator: () {},
        dashboardRebuilder: () {},
        widgetRefresher: () => widgetCalls += 1,
        shouldRefreshWidgets: () => true,
      );

      final result = await rebuilder.rebuildAfterBootstrapRestore();

      expect(widgetCalls, 1);
      expect(result.widgetsRefreshed, isTrue);
    });

    test('widget refresh is safely skipped on unsupported platforms', () async {
      var widgetCalls = 0;
      final rebuilder = DefaultPostRestoreRebuilder(
        providerInvalidator: () {},
        dashboardRebuilder: () {},
        widgetRefresher: () => widgetCalls += 1,
        shouldRefreshWidgets: () => false,
      );

      final result = await rebuilder.rebuildAfterBootstrapRestore();

      expect(widgetCalls, 0);
      expect(result.widgetsRefreshed, isFalse);
      expect(
        result.warnings,
        contains('Android widget refresh skipped on this platform.'),
      );
    });

    test('bootstrap restore invokes reminder reconciliation hooks', () async {
      var reminderCalls = 0;
      var prayerCalls = 0;
      final rebuilder = DefaultPostRestoreRebuilder(
        providerInvalidator: () {},
        dashboardRebuilder: () {},
        reminderRescheduler: () => reminderCalls += 1,
        prayerAlarmsRescheduler: () => prayerCalls += 1,
        shouldRefreshWidgets: () => false,
      );

      final result = await rebuilder.rebuildAfterBootstrapRestore();

      expect(reminderCalls, 1);
      expect(prayerCalls, 1);
      expect(result.remindersRescheduled, isTrue);
      expect(result.prayerAlarmsRescheduled, isTrue);
    });

    test(
      'reminder and prayer reschedule run when explicitly enabled',
      () async {
        var reminderCalls = 0;
        var prayerCalls = 0;
        final rebuilder = DefaultPostRestoreRebuilder(
          providerInvalidator: () {},
          dashboardRebuilder: () {},
          reminderRescheduler: () => reminderCalls += 1,
          prayerAlarmsRescheduler: () => prayerCalls += 1,
          shouldRefreshWidgets: () => false,
        );

        final result = await rebuilder.rebuildAfterRestore(
          const PostRestoreRebuildRequest(
            rebuildDashboardCache: false,
            rebuildHabitInsights: false,
            rescheduleReminders: true,
            reschedulePrayerRelativeAlarms: true,
            refreshAndroidWidgets: false,
            reloadProviders: false,
            reason: 'test_reminder_restore',
          ),
        );

        expect(reminderCalls, 1);
        expect(prayerCalls, 1);
        expect(result.remindersRescheduled, isTrue);
        expect(result.prayerAlarmsRescheduled, isTrue);
      },
    );
  });
}
