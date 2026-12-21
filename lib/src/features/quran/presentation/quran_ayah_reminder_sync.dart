import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/localization/background_l10n_loader.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../core/utils/app_number_formatter.dart';
import '../../reminders/data/quran_ayah_reminder_notifications.dart';
import '../../reminders/data/reminder_notification_service.dart';
import '../data/quran_reader_store.dart';
import '../domain/quran_models.dart';
import '../domain/quran_personal.dart';
import '../domain/surah_names.dart';
import 'quran_navigation.dart';

/// The notification of an ayah reminder, in the app's language:
/// "📖 আয়াতটি আবার পড়ার সময় হয়েছে", then "সূরা আল-ফাতিহা · আয়াত ২" and
/// a gentle line.
QuranAyahReminderNotice quranAyahReminderNotice(
  AppLocalizations l10n,
  QuranAyahReminder r,
) {
  final lang = l10n.localeName;
  final bangla = lang.startsWith('bn');
  final surah = bangla ? surahNameBn(r.ref.surah) : surahNameEn(r.ref.surah);
  final ayah = AppNumberFormatter.localizeDigits('${r.ref.ayah}', lang);
  return QuranAyahReminderNotice(
    reminderId: r.id,
    surah: r.ref.surah,
    ayah: r.ref.ayah,
    at: r.at,
    title: l10n.quranReminderNotificationTitle,
    body:
        '${l10n.quranReminderNotificationRef(l10n.quranSurahName(surah), ayah)}'
        '\n${l10n.quranReminderNotificationBody}',
  );
}

/// The ayah reminders to schedule now on this phone.
final quranAyahReminderPlanProvider =
    FutureProvider<List<QuranAyahReminderNotice>>((ref) async {
      final reminders = await ref.watch(quranAyahRemindersProvider.future);
      ref.watch(localeControllerProvider);
      // Sets the device time zone that `tz.local` stands for.
      await ref.read(reminderNotificationServiceProvider).initialize();
      final l10n = await loadBackgroundL10n(ref.read(appDatabaseProvider));
      final now = DateTime.now();
      return [
        for (final r in reminders)
          if (r.isActive(now)) quranAyahReminderNotice(l10n, r),
      ];
    });

/// Keeps this phone's scheduled ayah reminders equal to the user's list
/// (watched by the app root once onboarding is done).
final quranAyahReminderSyncProvider = Provider<void>((ref) {
  var running = false;
  List<QuranAyahReminderNotice>? waiting;

  Future<void> apply(List<QuranAyahReminderNotice> plan) async {
    if (running) {
      waiting = plan;
      return;
    }
    running = true;
    try {
      var next = plan;
      while (true) {
        final service = ref.read(reminderNotificationServiceProvider);
        await service.initialize();
        final l10n = await loadBackgroundL10n(ref.read(appDatabaseProvider));
        final channel = ReminderNotificationChannelLabels.fromL10n(l10n);
        await replaceQuranAyahReminderNotices(
          plugin: service.plugin,
          notices: next,
          channelName: channel.gentleName,
          channelDescription: channel.gentleDescription,
          exactAllowed: await service.checkExactAlarmPermission(),
          schedule: service.schedulePluginNotification,
        );
        final again = waiting;
        if (again == null) break;
        waiting = null;
        next = again;
      }
    } catch (error) {
      debugPrint('Quran ayah reminder sync failed: $error');
    } finally {
      running = false;
    }
  }

  ref.listen(quranAyahReminderPlanProvider, (_, next) {
    final plan = next.value;
    if (plan != null && !next.isLoading) unawaited(apply(plan));
  }, fireImmediately: true);
});

/// Opens the reader at the ayah when its reminder is tapped (also when
/// the tap started the app).
class QuranAyahReminderOpenListener extends StatefulWidget {
  const QuranAyahReminderOpenListener({required this.child, super.key});

  final Widget child;

  @override
  State<QuranAyahReminderOpenListener> createState() =>
      _QuranAyahReminderOpenListenerState();
}

class _QuranAyahReminderOpenListenerState
    extends State<QuranAyahReminderOpenListener> {
  @override
  void initState() {
    super.initState();
    quranAyahReminderOpenRequests.addListener(_open);
    if (quranAyahReminderOpenRequests.value != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _open());
    }
  }

  @override
  void dispose() {
    quranAyahReminderOpenRequests.removeListener(_open);
    super.dispose();
  }

  void _open() {
    final ayah = quranAyahReminderOpenRequests.value;
    if (!mounted || ayah == null) return;
    quranAyahReminderOpenRequests.value = null;
    openQuranReader(context, QuranRef(ayah.$1, ayah.$2), highlight: true);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
