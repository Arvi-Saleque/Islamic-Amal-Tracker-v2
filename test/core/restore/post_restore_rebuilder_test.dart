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

    test(
      'bootstrap restore invokes unified reminder reconciliation hook once',
      () async {
        var reminderCalls = 0;
        final rebuilder = DefaultPostRestoreRebuilder(
          providerInvalidator: () {},
          dashboardRebuilder: () {},
          reminderRescheduler: () => reminderCalls += 1,
          shouldRefreshWidgets: () => false,
        );

        final result = await rebuilder.rebuildAfterBootstrapRestore();

        expect(reminderCalls, 1);
        expect(result.remindersRescheduled, isTrue);
        expect(result.prayerAlarmsRescheduled, isFalse);
        expect(
          result.warnings.any(
            (w) => w.contains('Prayer alarm reschedule hook is unavailable'),
          ),
          isFalse,
        );
      },
    );

    test(
      'reminder pull changes invoke unified reminder reconciliation once',
      () async {
        var reminderCalls = 0;
        final rebuilder = DefaultPostRestoreRebuilder(
          providerInvalidator: () {},
          dashboardRebuilder: () {},
          reminderRescheduler: () => reminderCalls += 1,
          shouldRefreshWidgets: () => false,
        );

        final result = await rebuilder.rebuildAfterRestore(
          PostRestoreRebuildRequest.reminderPullChanges(),
        );

        expect(reminderCalls, 1);
        expect(result.remindersRescheduled, isTrue);
        expect(result.prayerAlarmsRescheduled, isFalse);
        expect(
          result.warnings.any(
            (w) => w.contains('Prayer alarm reschedule hook is unavailable'),
          ),
          isFalse,
        );
      },
    );

    test(
      'account generation guard stops remaining pull side effects',
      () async {
        var current = true;
        var reminderCalls = 0;
        var widgetCalls = 0;
        final rebuilder = DefaultPostRestoreRebuilder(
          providerInvalidator: () => current = false,
          reminderRescheduler: () => reminderCalls += 1,
          widgetRefresher: () => widgetCalls += 1,
          shouldRefreshWidgets: () => true,
        );

        await rebuilder.rebuildAfterRestore(
          PostRestoreRebuildRequest.reminderPullChanges(
            shouldContinue: () => current,
          ),
        );

        expect(reminderCalls, 0);
        expect(widgetCalls, 0);
      },
    );

    test(
      'explicitly setting reschedulePrayerRelativeAlarms still produces a warning if hook is missing',
      () async {
        final rebuilder = DefaultPostRestoreRebuilder(
          providerInvalidator: () {},
          dashboardRebuilder: () {},
          shouldRefreshWidgets: () => false,
        );

        final result = await rebuilder.rebuildAfterRestore(
          const PostRestoreRebuildRequest(
            rebuildDashboardCache: false,
            rebuildHabitInsights: false,
            rescheduleReminders: false,
            reschedulePrayerRelativeAlarms: true,
            refreshAndroidWidgets: false,
            reloadProviders: false,
            reason: 'test_future_prayer_alarms',
          ),
        );

        expect(result.remindersRescheduled, isFalse);
        expect(result.prayerAlarmsRescheduled, isFalse);
        expect(
          result.warnings,
          contains(
            'Prayer alarm reschedule hook is unavailable; prayer alarms were not restored in this phase.',
          ),
        );
      },
    );
  });
}
