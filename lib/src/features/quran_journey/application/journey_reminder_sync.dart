import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/localization/background_l10n_loader.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../core/utils/app_number_formatter.dart';
import '../../day_planner/domain/plan_block_time.dart';
import '../../day_planner/presentation/providers/day_planner_providers.dart';
import '../../home/presentation/providers/home_date_provider.dart';
import '../../quran/domain/surah_names.dart';
import '../../reminders/data/quran_journey_reminder_notifications.dart';
import '../../reminders/data/reminder_notification_service.dart';
import '../domain/journey_reminder_plan.dart';
import 'journey_controller.dart';

/// The words of a journey reminder (J4; the real texts go to the ARB
/// files with the J5 screens).
JourneyReminderTexts journeyReminderTexts(
  JourneyReminderNotice n, {
  required bool bangla,
  ReminderNotificationChannelLabels? channels,
}) {
  final lang = bangla ? 'bn' : 'en';
  String digits(Object v) => AppNumberFormatter.localizeDigits('$v', lang);
  final minutes = digits(((n.secondsLeft + 59) ~/ 60).clamp(1, 999));
  final goal = digits(((n.goalSeconds + 59) ~/ 60).clamp(1, 999));
  final p = n.position;
  final where = bangla
      ? 'সূরা ${surahNameBn(p.surah)}, আয়াত ${digits(p.ayah)} থেকে'
      : 'From ${surahNameEn(p.surah)}, ayah ${p.ayah}';
  final partial = n.variant == JourneyReminderVariant.partial;
  final line = bangla
      ? (partial ? 'আজ আর $minutes মিনিট বাকি' : 'আজকের লক্ষ্য $goal মিনিট')
      : (partial ? '$minutes min left today' : "Today's goal: $goal min");
  return JourneyReminderTexts(
    title: bangla ? '📖 আজকের কুরআন' : "📖 Today's Quran",
    body: '$line · $where',
    read: bangla
        ? (partial ? 'চালিয়ে যান' : 'পড়ুন')
        : (partial ? 'Continue' : 'Read'),
    listen: bangla ? 'শুনুন' : 'Listen',
    later: bangla ? '১০ মিনিট পরে' : 'In 10 min',
    // The channel already exists (the app's own silent, gentle or strong
    // reminders); its name here only matters if it doesn't yet.
    channelName: channels?.nameForId(journeyReminderChannel(n.style)) ?? '',
    channelDescription:
        channels?.descriptionForId(journeyReminderChannel(n.style)) ?? '',
  );
}

/// What gets scheduled now, with the days still open.
class JourneyReminderSchedule {
  const JourneyReminderSchedule(this.entries, this.openDays);

  final List<JourneyReminderEntry> entries;
  final Set<String> openDays;
}

/// Bumped to plan again (app comes back, a reminder was answered).
final journeyReminderReplanProvider = NotifierProvider<_Replan, int>(
  _Replan.new,
);

class _Replan extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

/// Prayer times of a day for the plan; null when they can't be read.
final journeyReminderPrayersProvider =
    FutureProvider.family<PrayerMinutes?, DateTime>((ref, day) async {
      try {
        final d = await ref.watch(plannerPrayerDayProvider(day).future);
        // Without a location the planner falls back to rough times: a
        // prayer-tied reminder is then left out rather than guessed.
        return d.estimated ? null : d.minutes;
      } catch (_) {
        return null;
      }
    });

/// The journey reminders this phone should have now.
final journeyReminderPlanProvider = FutureProvider<JourneyReminderSchedule>((
  ref,
) async {
  ref.watch(journeyReminderReplanProvider);
  final today = ref.watch(todayDateProvider);
  final view = ref.watch(journeyControllerProvider);
  final locale = ref.watch(localeControllerProvider);
  final bangla = (locale?.languageCode ?? 'bn') == 'bn';
  final state = view.journey;
  if (state == null || !state.config.reminder.enabled) {
    return const JourneyReminderSchedule([], {});
  }
  final prayers = <DateTime, PrayerMinutes?>{};
  for (var i = 0; i < journeyReminderDaysAhead; i++) {
    final day = DateTime(today.year, today.month, today.day + i);
    prayers[day] = await ref.watch(journeyReminderPrayersProvider(day).future);
  }
  final handled = await journeyReminderHandledDays();
  final l10n = await loadBackgroundL10n(ref.read(appDatabaseProvider));
  final channels = ReminderNotificationChannelLabels.fromL10n(l10n);
  final plan = planJourneyReminders(
    state: state,
    now: DateTime.now(),
    prayersOn: (d) => prayers[DateTime(d.year, d.month, d.day)],
    handledDays: handled,
    sessionOpen: view.live != null,
  );
  return JourneyReminderSchedule([
    for (final n in plan.notices)
      JourneyReminderEntry(
        n,
        journeyReminderTexts(n, bangla: bangla, channels: channels),
      ),
  ], plan.openDays);
});

/// Keeps this phone's journey reminders equal to the plan (watched by the
/// app root while the journey is a developer feature). Plans again when
/// the app comes back, so an answer given with the app closed counts.
final journeyReminderSyncProvider = Provider<void>((ref) {
  unawaited(ref.read(journeyControllerProvider.notifier).load());
  final lifecycle = AppLifecycleListener(
    onResume: () => ref.read(journeyReminderReplanProvider.notifier).bump(),
  );
  ref.onDispose(lifecycle.dispose);
  var running = false;
  JourneyReminderSchedule? waiting;
  List<JourneyReminderEntry>? applied;
  Set<String>? appliedOpen;

  Future<void> apply(JourneyReminderSchedule plan) async {
    if (running) {
      waiting = plan;
      return;
    }
    running = true;
    try {
      var next = plan;
      while (true) {
        final same =
            applied != null &&
            appliedOpen != null &&
            _sameList(applied!, next.entries) &&
            appliedOpen!.length == next.openDays.length &&
            appliedOpen!.containsAll(next.openDays);
        if (!same) {
          final service = ref.read(reminderNotificationServiceProvider);
          await service.initialize();
          await replaceJourneyReminderNotices(
            plugin: service.plugin,
            entries: next.entries,
            openDays: next.openDays,
            exactAllowed: await service.checkExactAlarmPermission(),
            schedule: service.schedulePluginNotification,
          );
          applied = next.entries;
          appliedOpen = next.openDays;
        }
        final again = waiting;
        if (again == null) break;
        waiting = null;
        next = again;
      }
    } catch (error) {
      debugPrint('Quran journey reminder sync failed: $error');
    } finally {
      running = false;
    }
  }

  ref.listen(journeyReminderPlanProvider, (_, next) {
    final plan = next.value;
    if (plan != null && !next.isLoading) unawaited(apply(plan));
  }, fireImmediately: true);
});

bool _sameList(List<JourneyReminderEntry> a, List<JourneyReminderEntry> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Opens the journey when a reminder is answered; for "listen" the
/// [onListen] callback starts the recitation (the tap is the person's
/// own start). Also when the tap started the app.
class QuranJourneyReminderOpenListener extends StatefulWidget {
  const QuranJourneyReminderOpenListener({
    required this.child,
    required this.onOpen,
    super.key,
  });

  final Widget child;

  /// Called with the answered reminder on the next frame.
  final void Function(BuildContext context, JourneyReminderOpen open) onOpen;

  @override
  State<QuranJourneyReminderOpenListener> createState() =>
      _QuranJourneyReminderOpenListenerState();
}

class _QuranJourneyReminderOpenListenerState
    extends State<QuranJourneyReminderOpenListener> {
  @override
  void initState() {
    super.initState();
    quranJourneyReminderOpenRequests.addListener(_open);
    if (quranJourneyReminderOpenRequests.value != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _open());
    }
  }

  @override
  void dispose() {
    quranJourneyReminderOpenRequests.removeListener(_open);
    super.dispose();
  }

  void _open() {
    final open = quranJourneyReminderOpenRequests.value;
    if (!mounted || open == null) return;
    quranJourneyReminderOpenRequests.value = null;
    widget.onOpen(context, open);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
